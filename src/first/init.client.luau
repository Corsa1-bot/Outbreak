-- The join loader (2026-12-14, user: "when player first loads a map it takes a long time ... invisible before loading").
-- Runs from the first frame (ReplicatedFirst), replaces Roblox's default screen (and the teleport screen, same look) and
-- holds until, in order:
--   JOINING           game:IsLoaded()
--   LOADING MAP       game server: the area round the spawn is streamed (RequestStreamAroundAsync on workspace attr
--                     LoadFocus, Services/GameServer); lobby: the client has booted (Main sets ReplicatedFirst attr
--                     ClientBooted) so the menu exists to fade into
--   LOADING TEXTURES  ContentProvider:PreloadAsync of every mesh / texture / decal within RADIUS of that spot
--                     (the menu scene in the lobby, attr MenuFocus) + the shown UI's images, nearest first, fetched / total on screen
--   READY             fade out; a game server is told (remote ClientReady) and starts the round once the squad is in
-- Never stuck: steps 2-3 stop at CAP s after the loader started; SKIP shows after SKIP_AT s. Never over a match: our own
-- character spawning ends it at once. Studio: workspace attr DevLoad = true runs the game-server path in a Studio Play;
-- the timings land in ReplicatedFirst attr LoaderTimes + the output ("[Loader] ...").
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Screen = require(script.Screen)

local CAP = 25 -- s after start: stop waiting for streaming / textures
local SKIP_AT = 10
local RADIUS = 110 -- studs round the spawn / menu camera (the spawn fly-in's wide shot starts 72 out)
local FADE = 0.6
local BLACKWELL_PLACE = 101407940904614 -- fallback only; Config/Play.Maps is the source

local T0 = os.clock()
local player = Players.LocalPlayer
local times = {}
local function mark(name)
	times[name] = math.floor((os.clock() - T0) * 100) / 100
end

-- the map, as early as we can know it: the teleport screen we arrived with carries it; else TeleportData / place id
local arriving = TeleportService:GetArrivingTeleportGui()
local mapInfo = nil
if arriving and arriving:GetAttribute("MapName") then
	mapInfo = { Id = arriving:GetAttribute("Map"), Name = arriving:GetAttribute("MapName"), Image = arriving:GetAttribute("MapImage") }
end

local screen = Screen.new(mapInfo)
screen.gui.Parent = player:WaitForChild("PlayerGui")
if arriving then
	arriving:Destroy()
end
ReplicatedFirst:RemoveDefaultLoadingScreen()

local finished = false
local skipped = false
screen.skip.Activated:Connect(function()
	skipped = true
end)

-- JOINING -------------------------------------------------------------------------------------------------------------
task.spawn(function()
	-- no number to show before Loaded: ease the bar toward 20% so it's alive, never past it
	while not game:IsLoaded() and not finished do
		screen:setStep(1, 0.2 - 0.2 * math.exp(-(os.clock() - T0) / 4), nil)
		task.wait(0.1)
	end
end)
if not game:IsLoaded() then
	game.Loaded:Wait()
end
mark("loaded")

-- what kind of server: "Game" (reserved match server), "Lobby" / "Studio" (menu)
local mode = workspace:GetAttribute("ServerMode")
local t = os.clock()
while not mode and os.clock() - t < 10 do
	task.wait(0.1)
	mode = workspace:GetAttribute("ServerMode")
end
local isGame = mode == "Game" or (RunService:IsStudio() and workspace:GetAttribute("DevLoad") == true)

-- the map card from Config/Play now that ReplicatedStorage is here (when the teleport screen didn't bring it)
if isGame and not mapInfo then
	local ok, Play = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Play"))
	end)
	if ok then
		local data = TeleportService:GetLocalPlayerTeleportData()
		local id = type(data) == "table" and data.map or nil
		for _, m in Play.Maps do
			if m.Id and (m.Id == id or (not id and (m.MapPlaceId == game.PlaceId or (m.MapPlaceId == nil and game.PlaceId ~= BLACKWELL_PLACE)))) then
				mapInfo = { Id = m.Id, Name = m.Name, Image = m.Image }
				break
			end
		end
		if mapInfo then
			screen:setMap(mapInfo)
		end
	end
end

local function timeLeft()
	return CAP - (os.clock() - T0)
end
local function shouldStop()
	return finished or skipped or timeLeft() <= 0 or player.Character ~= nil
end

-- SKIP after SKIP_AT; our character spawning (a match under us) ends the screen at once
task.delay(math.max(0, SKIP_AT - (os.clock() - T0)), function()
	if not finished then
		screen.skip.Visible = true
	end
end)

-- LOADING MAP -----------------------------------------------------------------------------------------------------------
screen:setStep(2, 0.22, nil)
local focus: Vector3? = nil
if isGame then
	local f = workspace:GetAttribute("LoadFocus")
	local w0 = os.clock()
	while typeof(f) ~= "Vector3" and os.clock() - w0 < 5 and not shouldStop() do
		task.wait(0.1)
		f = workspace:GetAttribute("LoadFocus")
	end
	focus = if typeof(f) == "Vector3" then f else nil
	if focus and workspace.StreamingEnabled and not shouldStop() then
		local done = false
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(focus :: Vector3, math.max(1, timeLeft()))
			end)
			done = true
		end)
		while not done and not shouldStop() do
			screen:setStep(2, 0.22 + 0.15 * (1 - math.exp(-(os.clock() - T0) / 3)), nil)
			task.wait(0.1)
		end
	end
else
	-- lobby: wait for Main to build the menu (and the menu camera to sit at the fire)
	while not ReplicatedFirst:GetAttribute("ClientBooted") and not shouldStop() do
		task.wait(0.1)
	end
	-- the menu scene (World/MenuScene, built client-side far above the map) says where it is; the map itself is hidden
	-- in the lobby, so it isn't preloaded here
	local f = ReplicatedFirst:GetAttribute("MenuFocus")
	focus = if typeof(f) == "Vector3" then f else nil
end
mark("map")

-- LOADING TEXTURES --------------------------------------------------------------------------------------------------
-- content ids of everything near the focus (+ the visible UI): one instance per new id, nearest first
local CONTENT = {
	MeshPart = { "MeshId", "TextureID" },
	SpecialMesh = { "MeshId", "TextureId" },
	SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" },
	Decal = { "Texture" },
	Texture = { "Texture" },
	ImageLabel = { "Image" },
	ImageButton = { "Image" },
	ParticleEmitter = { "Texture" },
}
local seen, items, total = {}, {}, 0
local function consider(d: Instance, dist: number)
	for class, props in CONTENT do
		if d:IsA(class) then
			local fresh = false
			for _, prop in props do
				local ok, id = pcall(function()
					return (d :: any)[prop]
				end)
				if ok and type(id) == "string" and id ~= "" and not seen[id] then
					seen[id] = true
					total += 1
					fresh = true
				end
			end
			if fresh then
				table.insert(items, { d, dist })
			end
			return
		end
	end
end
local function partOf(d: Instance): BasePart?
	if d:IsA("BasePart") then
		return d
	end
	local p = d.Parent
	return if p and p:IsA("BasePart") then p else nil
end
if focus then
	local all = workspace:GetDescendants()
	for i, d in all do
		local p = partOf(d)
		if p then
			local dist = (p.Position - focus).Magnitude - p.Size.Magnitude * 0.5
			if dist < RADIUS then
				consider(d, math.max(dist, 0))
			end
		end
		if i % 3000 == 0 then
			task.wait()
		end
	end
end
-- the UI on screen now (the menu's home page / the arrival page): images shown all the way up only (hidden pages and
-- shop tiles are Client/Preload's background jobs)
local function shown(o: Instance): boolean
	local x: Instance? = o
	while x and x:IsA("GuiObject") do
		if not x.Visible then
			return false
		end
		x = x.Parent
	end
	return true
end
for _, g in player.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") and g.Enabled and g ~= screen.gui then
		for _, d in g:GetDescendants() do
			if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and shown(d) then
				consider(d, -1)
			end
		end
	end
end
table.sort(items, function(a, b)
	return a[2] < b[2]
end)
local list = table.create(#items)
for i, it in items do
	list[i] = it[1]
end

local got = 0
local preloadDone = false
task.spawn(function()
	pcall(function()
		local counted = {}
		ContentProvider:PreloadAsync(list, function(id)
			if not counted[id] then
				counted[id] = true
				got += 1
			end
		end)
	end)
	preloadDone = true
end)
while not preloadDone and not shouldStop() do
	local k = if total > 0 then math.min(got, total) / total else 1
	screen:setStep(3, 0.4 + 0.58 * k, ("%d / %d"):format(math.min(got, total), total))
	task.wait(0.05)
end
mark("textures")

-- READY -----------------------------------------------------------------------------------------------------------------
finished = true
local why = if skipped then "skip" elseif preloadDone then "ready" elseif timeLeft() <= 0 then "timeout" else "spawned"
screen:setStep(4, 1, if total > 0 then ("%d / %d"):format(math.min(got, total), total) else nil)
times.assets, times.fetched, times.mode, times.why = total, math.min(got, total), if isGame then "game" else "lobby", why
ReplicatedFirst:SetAttribute("LoaderTimes", game:GetService("HttpService"):JSONEncode(times))
ReplicatedFirst:SetAttribute("LoaderDone", true) -- Client/Preload starts its background jobs after this
print(("[Loader] %s %.2f s after start (loaded %.2f, map %.2f, textures %.2f; %d/%d assets, %s, streaming %s)"):format(
	why, os.clock() - T0, times.loaded, times.map, times.textures, times.fetched, total, times.mode, tostring(workspace.StreamingEnabled)))

-- a game server starts the round once everyone has said this (Services/GameServer, capped there too)
if mode == "Game" then
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
		local r = remotes and remotes:WaitForChild("ClientReady", 10)
		if r then
			(r :: RemoteEvent):FireServer()
		end
	end)
end

task.wait(if why == "spawned" or why == "skip" then 0 else 0.25)
screen:fadeOut(if why == "spawned" then 0.25 else FADE)
