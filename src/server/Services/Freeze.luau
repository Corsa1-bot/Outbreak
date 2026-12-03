-- Admin FREEZE ROUND (user 2026-12-02: "add admin command to freeze round"). Workspace attr Frozen = true while on:
-- no new zombies spawn (Zombies.runRound + boss summons wait), every zombie's root is anchored and its animations
-- paused, the brains stand still (Zombie/Brain, Zombie/Boss), nobody takes damage (Survivors.hurt), bleed-out and the
-- round timers hold (Freeze.wait), and the stuck watchdog keeps its clock fresh. Off: everything picks up where it was.
-- Cleared on its own when the match leaves Playing.
local RunService = game:GetService("RunService")

local Freeze = {}

local held = {} -- root -> true: anchored by the freeze (so only those are let go again)
local paused = {} -- AnimationTrack -> its speed before the freeze

function Freeze.on(): boolean
	return workspace:GetAttribute("Frozen") == true
end

-- task.wait(t) that only counts time while the round is NOT frozen (round cards, spawn gaps, upgrade picks)
function Freeze.wait(t: number)
	local left = t
	while left > 0 do
		local dt = task.wait(math.min(left, 0.1))
		if not Freeze.on() then
			left -= dt
		end
	end
end

-- yields while frozen
function Freeze.hold()
	while Freeze.on() do
		task.wait(0.1)
	end
end

local function grip()
	local folder = workspace:FindFirstChild("Zombies")
	for _, z in folder and folder:GetChildren() or {} do
		local hum = z:FindFirstChildOfClass("Humanoid")
		local root = z:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			if not root.Anchored then
				root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				root.Anchored = true
				held[root] = true
			end
			local animator = hum:FindFirstChildOfClass("Animator")
			for _, track in animator and animator:GetPlayingAnimationTracks() or {} do
				if paused[track] == nil then
					paused[track] = track.Speed
				end
				if track.Speed ~= 0 then
					track:AdjustSpeed(0)
				end
			end
		end
	end
end

local function release()
	for root in held do
		local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and root:IsDescendantOf(workspace) then
			root.Anchored = false
			pcall(root.SetNetworkOwner, root, nil)
		end
	end
	table.clear(held)
	for track, speed in paused do
		if track.IsPlaying then
			track:AdjustSpeed(speed)
		end
	end
	table.clear(paused)
end

function Freeze.set(on: boolean)
	if on and workspace:GetAttribute("GameState") ~= "Playing" then
		return false
	end
	workspace:SetAttribute("Frozen", on or nil)
	return true
end

function Freeze.start()
	workspace:SetAttribute("Frozen", nil)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			workspace:SetAttribute("Frozen", nil)
		end
	end)
	workspace:GetAttributeChangedSignal("Frozen"):Connect(function()
		if Freeze.on() then
			grip()
		else
			release()
		end
	end)
	-- keep everything gripped: a pounce / vault that ends mid-freeze lets go of its root, a boss's next form bursts up
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.2 then
			acc = 0
			if Freeze.on() then
				grip()
			end
		end
	end)
end

return Freeze
