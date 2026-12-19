-- The join loader (2026-12-14, user: "when player first loads a map it takes a long time ... invisible before loading";
-- 2026-12-19, user: "make the main screen load at least fast ... the rest ... can happen as player is on that main
-- screen", "the skip button doesnt even work, shows player a broken main menu screen then the ready screen").
-- Runs from the first frame (ReplicatedFirst), replaces Roblox's default screen (and the teleport screen, same look) and
-- holds until, in order:
--   JOINING           game:IsLoaded() (the place's instances replicated: nothing can be skipped before this)
--   LOADING MAP       lobby: Client/Main's FIRST step is up (ReplicatedFirst attr MenuReady: the menu + its campfire
--                     scene; the shop, HUD and map modules load later, while the player is on the menu)
--                     game server: the area round the spawn is streamed (workspace attr LoadFocus, Services/GameServer)
--   LOADING TEXTURES  ContentProvider:PreloadAsync, nearest first, fetched / total on screen.
--                     lobby: the menu scene + the menu's shown images (images capped at UI_CAP s: they fade in)
--                     game server: every mesh / texture within RADIUS of the spawn; the screen waits only for the CORE
--                     ring (what the spawn fly-in sees first), the rest keeps fetching behind the arrival screen
--   READY             game server: also Client/Main fully booted (ClientBooted); fade out into the arrival screen
--                     GETTING READY (never the lobby home), tell the server ClientReady (it starts the round once the
--                     squad is in)
-- SKIP (after Loaded, SKIP_AT s in) ends the texture wait at once; never stuck: every wait stops at CAP s; our own
-- character spawning (a match under us) ends it at once. Studio: workspace attr DevLoad = true runs the game-server
-- path in a Studio Play; timings land in ReplicatedFirst attrs LoaderTimes (+ Client/Main's BootTimes, same clock:
-- attr LoaderT0) and the output ("[Loader] ...", "[Boot] ...").
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Screen = require(script.Screen)

local CAP = 20 -- s after start: stop waiting for streaming / textures / the client boot
local SKIP_AT = 6 -- s after start (and only once Loaded: before that there is nothing a skip could cut)
local RADIUS = 110 -- studs round the spawn fetched nearest first (the spawn fly-in's wide shot starts 72 out)
local CORE = 72 -- studs: the screen waits for these; the rest of RADIUS fetches behind the arrival screen
local UI_CAP = 1.5 -- s (lobby): the menu's own images get this long after the scene is in, then fade in on their own
local FADE = 0.6
local BLACKWELL_PLACE = 101407940904614 -- fallback only; Config/Play.Maps is the source

local T0 = os.clock()
ReplicatedFirst:SetAttribute("LoaderT0", T0) -- Client/Main stamps BootTimes on the same clock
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
	screen.skip.Text = "..."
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

-- SKIP from here on (SKIP_AT s after start at the earliest)
task.delay(math.max(0, SKIP_AT - (os.clock() - T0)), function()
	if not finished then
		screen.skip.Visible = true
	end
end)

-- what kind of server: "Game" (reserved match server), "Lobby" / "Studio" (menu)
local mode = workspace:GetAttribute("ServerMode")
local t = os.clock()
while not mode and os.clock() - t < 5 do
	task.wait()
	mode = workspace:GetAttribute("ServerMode")
end
local isGame = mode == "Game" or (RunService:IsStudio() and workspace:GetAttribute("DevLoad") == true)
if not isGame then
	-- lobby: look at the empty sky over the menu scene (World/MenuScene's spot, y 4200) from now on. The default camera
	-- looked at the whole map, and its first frames took 0.8-1.4 s each to draw behind this screen (Studio, the Lab map),
	-- holding up the menu
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 4204, -13), Vector3.new(0, 4203, 0))
end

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
local function spawned()
	return player.Character ~= nil
end
-- the waits a SKIP cuts short
local function shouldStop()
	return finished or skipped or timeLeft() <= 0 or spawned()
end

-- LOADING MAP -----------------------------------------------------------------------------------------------------------
screen:setStep(2, 0.22, nil)
local focus: Vector3? = nil
local scanRoot: Instance = workspace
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
	-- lobby: wait for Client/Main's FIRST step (the menu + the campfire scene; a skip can't show a menu that isn't
	-- there, so this one isn't skippable, only capped)
	while not ReplicatedFirst:GetAttribute("MenuReady") and timeLeft() > 0 and not spawned() do
		task.wait()
	end
	-- the menu scene (World/MenuScene, built client-side far above the map) says where it is; the map itself is never
	-- seen from the menu, so only the scene's folder is scanned
	local f = ReplicatedFirst:GetAttribute("MenuFocus")
	focus = if typeof(f) == "Vector3" then f else nil
	scanRoot = workspace:FindFirstChild("MenuSceneWorld") or workspace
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
local seen, items = {}, {}
local function consider(d: Instance, dist: number)
	for class, props in CONTENT do
		if d:IsA(class) then
			local fresh = {}
			for _, prop in props do
				local ok, id = pcall(function()
					return (d :: any)[prop]
				end)
				if ok and type(id) == "string" and id ~= "" and not seen[id] then
					seen[id] = true
					table.insert(fresh, id)
				end
			end
			if #fresh > 0 then
				table.insert(items, { d, dist, fresh })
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
	local all = scanRoot:GetDescendants()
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
-- the UI on screen now (the menu's home page / the arrival page): images shown all the way up only (hidden pages, the
-- pass + mini shop and shop tiles come later: Client/Main's MATCH step + Client/Preload's background jobs)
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
-- three fetches, nearest first: NEED (lobby: the scene; game: the CORE ring) is what the screen waits for, UI (the
-- shown images) only up to UI_CAP after NEED (lobby), REST (the ring past CORE) fetches behind the arrival screen.
-- Each is its own PreloadAsync, so "done" never depends on matching content-id strings.
table.sort(items, function(a, b)
	return a[2] < b[2]
end)
local needList, uiList, restList = {}, {}, {}
local needN, uiN, total = 0, 0, 0
for _, it in items do
	local n = #it[3]
	total += n
	if it[2] < 0 then
		table.insert(uiList, it[1])
		uiN += n
	elseif not isGame or it[2] < CORE then
		table.insert(needList, it[1])
		needN += n
	else
		table.insert(restList, it[1])
	end
end
local function fetch(list, onId)
	if #list == 0 then
		return
	end
	pcall(function()
		local counted = {}
		ContentProvider:PreloadAsync(list, function(id)
			if not counted[id] then
				counted[id] = true
				onId()
			end
		end)
	end)
end
local got, gotNeed, gotUi = 0, 0, 0
local needDone, uiDone = false, false
task.spawn(function()
	fetch(needList, function()
		gotNeed += 1
		got += 1
	end)
	needDone = true
	fetch(restList, function()
		got += 1
	end)
end)
task.spawn(function()
	fetch(uiList, function()
		gotUi += 1
		got += 1
	end)
	uiDone = true
end)
local needAt = nil -- when NEED was in (the UI's own cap counts from here)
while not shouldStop() do
	if needDone then
		needAt = needAt or os.clock()
		if isGame or uiDone or os.clock() - needAt > UI_CAP then
			break
		end
	end
	local shownN = if isGame then needN else needN + uiN
	local shownGot = math.min(if isGame then gotNeed else gotNeed + gotUi, shownN)
	local k = if shownN > 0 then shownGot / shownN else 1
	screen:setStep(3, 0.4 + 0.55 * k, ("%d / %d"):format(shownGot, shownN))
	task.wait(0.05)
end
mark("textures")

-- a game server: Client/Main fully booted (HUD, combat, map modules) before the round may start under us. A skip
-- doesn't wait for it here (the arrival screen is up from Main's first step); ClientReady below still does.
if isGame then
	while not ReplicatedFirst:GetAttribute("ClientBooted") and not shouldStop() do
		screen:setStep(3, 0.97, nil)
		task.wait()
	end
	-- never fade into nothing: Main's first step (the arrival screen) at least, capped
	local w0 = os.clock()
	while not ReplicatedFirst:GetAttribute("MenuReady") and os.clock() - w0 < 5 and not spawned() do
		task.wait()
	end
end
mark("booted")

-- READY -----------------------------------------------------------------------------------------------------------------
finished = true
local why = if skipped then "skip" elseif spawned() then "spawned" elseif timeLeft() <= 0 then "timeout" else "ready"
screen:setStep(4, 1, nil)
times.assets, times.need, times.fetched = total, needN, got
times.mode, times.why = if isGame then "game" else "lobby", why
ReplicatedFirst:SetAttribute("LoaderTimes", game:GetService("HttpService"):JSONEncode(times))
ReplicatedFirst:SetAttribute("LoaderDone", true) -- Client/Preload starts its background jobs after this
print(("[Loader] %s %.2f s after start (loaded %.2f, map %.2f, textures %.2f, booted %.2f; need %d/%d, all %d/%d, %s, streaming %s)"):format(
	why, os.clock() - T0, times.loaded, times.map, times.textures, times.booted, math.min(gotNeed, needN), needN, got, total,
	times.mode, tostring(workspace.StreamingEnabled)))

-- a game server starts the round once everyone has said this (Services/GameServer, capped there too); after a skip,
-- only once this client has booted (capped)
if mode == "Game" then
	task.spawn(function()
		local w0 = os.clock()
		while not ReplicatedFirst:GetAttribute("ClientBooted") and os.clock() - w0 < 15 do
			task.wait(0.1)
		end
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
		local r = remotes and remotes:WaitForChild("ClientReady", 10)
		if r then
			(r :: RemoteEvent):FireServer()
		end
	end)
end

task.wait(if why == "spawned" or why == "skip" then 0 else 0.15)
screen:fadeOut(if why == "spawned" then 0.25 else FADE)
