-- Zombie level of detail, drawn on this client only (user 2026-12-03: "just make sure its still detailed when close or
-- within good eye distance !!"). Up to NEAR studs from the camera a zombie is exactly as built. Further off, its small
-- detail parts (teeth, fangs, rips, buckles, drool, wounds: under DETAIL studs on every side, 10-105 of a body's 63-154
-- parts) fade out over the FADE band, so they stop costing a draw each; at that range they are a pixel or two. The
-- neon eyes stay, and so does everything that isn't tiny, so the silhouette and the glow never change.
-- Looks only: LocalTransparencyModifier doesn't touch hitboxes, raycasts or the server. Bosses are left alone.
-- Also: each client copy gets the same unused Humanoid states switched off as the server rig (Shared/Modules/Zombies;
-- a zombie can be client-owned for a moment before Zombie/Mover claims it back), and its Animator keeps the engine's
-- animation LOD on (PreferLodEnabled: far / off-screen zombies' clips are stepped less often by Roblox itself).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Ragdolls = require(script.Parent.Ragdolls)
local Quality = require(script.Parent.Parent.FX.Quality)

local NEAR = 90 -- studs: closer zombies are drawn in full
local FADE = 20 -- studs over which the detail fades out past NEAR
local DETAIL = 0.7 -- studs: parts smaller than this on every side are detail (= Zombie/Rig's no-shadow size)
local EVERY = 0.1 -- s between passes

local ZombieLod = {}
local me = game:GetService("Players").LocalPlayer
local studio = RunService:IsStudio() -- (Studio: player attr DevNoLod = true draws every zombie in full, for A/B tests)
local live = {} -- model -> { parts = { BasePart }, root = BasePart, shown = number }

local function isDetail(d: Instance): boolean
	if not d:IsA("BasePart") or d.Transparency >= 1 or d.Name == "HumanoidRootPart" or d.Name:match("Eye$") then
		return false
	end
	local s = d.Size
	return math.max(s.X, s.Y, s.Z) < DETAIL
end

local function setShown(rec, v: number)
	rec.shown = v
	local hide = 1 - v
	for i = #rec.parts, 1, -1 do
		local p = rec.parts[i]
		if p.Parent and p:IsDescendantOf(rec.model) then
			p.LocalTransparencyModifier = hide
		else
			-- (a severed limb flies off as its own gib model: shown in full from then on)
			p.LocalTransparencyModifier = 0
			table.remove(rec.parts, i)
		end
	end
end

local function add(z: Instance)
	if not z:IsA("Model") or live[z] then
		return
	end
	local rec = { model = z, parts = {}, shown = 1 }
	live[z] = rec
	for _, d in z:GetDescendants() do
		if isDetail(d) then
			table.insert(rec.parts, d)
		end
	end
	rec.conn = z.DescendantAdded:Connect(function(d) -- (wounds, streamed parts)
		if isDetail(d) then
			table.insert(rec.parts, d)
			if not Ragdolls.owns(z) then
				d.LocalTransparencyModifier = 1 - rec.shown
			end
		end
	end)
	task.defer(function()
		local hum = z:FindFirstChildOfClass("Humanoid") or z:WaitForChild("Humanoid", 5)
		if hum and hum:IsA("Humanoid") then
			ZombieUtil.trimStates(hum)
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				animator.PreferLodEnabled = true
			end
		end
	end)
end

local function remove(z: Instance)
	local rec = live[z]
	live[z] = nil
	if rec then
		rec.conn:Disconnect()
	end
end

-- how much detail to show at distance d: 1 up to NEAR, easing to 0 at NEAR + FADE (both x0.6 in Performance mode,
-- Quality.distanceScale; full distances with it off)
function ZombieLod.shown(d: number): number
	local k = Quality.distanceScale()
	local u = math.clamp((d - NEAR * k) / (FADE * k), 0, 1)
	return 1 - u * u * (3 - 2 * u)
end

function ZombieLod.start()
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(remove)
	for _, z in folder:GetChildren() do
		add(z)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < EVERY then
			return
		end
		acc = 0
		local at = workspace.CurrentCamera.CFrame.Position
		for z, rec in live do
			if Ragdolls.owns(z) then
				-- (#501: the killer's local ragdoll copy is drawn and this body hidden; Ragdolls saved our values and puts
				-- them back when it hands over, so nothing is written here meanwhile)
				continue
			end
			local root = rec.root
			if not root or not root.Parent then
				root = z:FindFirstChild("HumanoidRootPart") or z.PrimaryPart
				rec.root = root
			end
			local want = 1
			if root and not z:GetAttribute("Boss") and not (studio and me:GetAttribute("DevNoLod")) then
				want = ZombieLod.shown((root.Position - at).Magnitude)
			end
			-- (written only when it changes enough to see: a body walking through the band gets ~10 small steps)
			if want ~= rec.shown and (want == 0 or want == 1 or math.abs(want - rec.shown) > 0.05) then
				setShown(rec, want)
			end
		end
	end)
end

return ZombieLod
