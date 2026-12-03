-- Zombie motion on screen. The server owns and steers every zombie; Roblox interpolates a server-owned body between the
-- updates it receives, and that is what every client draws while a zombie walks.
--
-- History: #480 drew each zombie 0.1 s in the past, blended between server snapshots, by writing its root's CFrame
-- every frame. Measured in Studio (2026-12-03), that write fights Roblox's own interpolation (it eases from wherever the
-- part is): the boss crawled or froze for seconds and then jumped (#487 took bosses out), and a clean side-by-side on a
-- walking horde (perf-qol, same horde, on-screen zombies more than 6 studs off, 2.5 s windows) showed it for normal
-- zombies too: with the blend they moved on 0% and 50% of frames, left to Roblox on 100% and 100%. So walking zombies
-- are left alone now (and the per-frame write of ~70-part bodies, 0.3 ms a frame, is gone with it).
--
-- What is still drawn here, for bosses only:
--   * leaps, hops and window breaches (anchored root, whose replicated CFrames arrive in steps and are NOT interpolated)
--     are drawn on the server's own arc from the BossLeap* attrs (Zombie/Boss leap); normal zombies' pounces are
--     World/Leaps;
--   * his facing eases round (the server snaps him to face you before a smash or a slam): bossTurn gives the boss pose
--     driver a turn to lay on his Root joint, so the body turns heavily while the root itself is left alone.
local RunService = game:GetService("RunService")

local ZombieSmooth = {}

local TURN_RATE = 9 -- boss facing: how fast the drawn yaw follows (1/s)
local TURN_MAX = math.rad(260) -- boss facing: at most this per s (a 90 deg snap reads as a ~0.4 s heavy turn)
local yaws = setmetatable({}, { __mode = "k" }) -- boss root -> the yaw drawn last frame

local function yawOf(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

-- the server's leap arc (Zombie/Boss leap), or nil when he isn't leaping
local function leapAt(z: Model): CFrame?
	local at = z:GetAttribute("BossLeapAt")
	local from, to, look = z:GetAttribute("BossLeapFrom"), z:GetAttribute("BossLeapTo"), z:GetAttribute("BossLeapLook")
	local apex, time = z:GetAttribute("BossLeapApex"), z:GetAttribute("BossLeapTime")
	if type(at) ~= "number" or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" or typeof(look) ~= "Vector3"
		or type(apex) ~= "number" or type(time) ~= "number" or time <= 0 then
		return nil
	end
	local a = math.clamp((workspace:GetServerTimeNow() - at) / time, 0, 1)
	local pos = from:Lerp(to, a) + Vector3.new(0, 4 * apex * a * (1 - a), 0)
	return CFrame.lookAt(pos, pos + look)
end

-- Boss pose driver hook (Boss/init -> Modules/BossPose): the turn, in root space, that puts his body at the eased yaw.
function ZombieSmooth.bossTurn(root: BasePart, dt: number): CFrame?
	if root.Anchored then
		return nil -- a leap faces one way throughout (drawn above); the yaw was set from it
	end
	local want = yawOf(root.CFrame)
	local yaw = yaws[root] or want
	local diff = (want - yaw + math.pi) % (2 * math.pi) - math.pi
	local step = diff * (1 - math.exp(-TURN_RATE * dt))
	step = math.clamp(step, -TURN_MAX * dt, TURN_MAX * dt)
	yaw += step
	yaws[root] = yaw
	local off = (yaw - want + math.pi) % (2 * math.pi) - math.pi
	if math.abs(off) < 1e-3 then
		return nil
	end
	return CFrame.Angles(0, off, 0)
end

function ZombieSmooth.start()
	task.spawn(ZombieSmooth.run)
end

function ZombieSmooth.run()
	local folder = workspace:WaitForChild("Zombies")
	local bosses = {} -- boss model -> true (only they are looked at every frame)
	local function watch(z)
		if z:GetAttribute("Boss") ~= nil then
			bosses[z] = true
		end
	end
	local function add(z)
		watch(z)
		-- (the Boss attr may land just after the model)
		z:GetAttributeChangedSignal("Boss"):Connect(function()
			watch(z)
		end)
	end
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(z)
		bosses[z] = nil
	end)
	for _, z in folder:GetChildren() do
		add(z)
	end
	RunService:BindToRenderStep("ZombieSmooth", Enum.RenderPriority.First.Value, function()
		for z in bosses do
			local root = z:FindFirstChild("HumanoidRootPart")
			local hum = z:FindFirstChildOfClass("Humanoid")
			local arc = root and root.Anchored and hum and hum.Health > 0 and leapAt(z)
			if arc then
				root.CFrame = arc
				yaws[root] = yawOf(arc)
			end
		end
	end)
end

return ZombieSmooth
