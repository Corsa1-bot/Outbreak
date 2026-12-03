-- Smooth zombie motion on screen. The server owns and steers every zombie; their positions reach each client ~20-40
-- times a second, unevenly (more so in co-op, user 2026-12-02: "zombies are lagging if the other player is rendering
-- them, they need to look the same on both screens at a VERY smooth dynamic"). Guessing ahead along the last velocity
-- (the old way) jittered whenever an update came late or the zombie turned. Now each zombie is drawn a fixed DELAY in
-- the past, blended between the two server snapshots either side of that moment: every client shows the same smooth
-- path, whatever its ping. Only when the snapshots run out (a long stall) is it carried on briefly along the last one.
--
-- Bosses (user 2026-12-02: "smoothen out the boss movement mainly round 10") are NOT written here while they walk:
-- measured in Studio (2026-12-03), writing the root's CFrame every frame fights Roblox's own interpolation of a
-- server-owned body (it eases from wherever the part is), so the drawn boss crawled or froze for seconds and then
-- jumped, while untouched it moved on 181 of 182 frames. Instead:
--   * leaps, hops and window breaches (anchored root, whose replicated CFrames arrive in steps and are NOT interpolated)
--     are drawn on the server's own arc from the BossLeap* attrs (Zombie/Boss leap);
--   * his facing eases round (the server snaps him to face you before a smash or a slam): bossTurn gives the boss pose
--     driver a turn to lay on his Root joint, so the body turns heavily while the root itself is left alone.
local RunService = game:GetService("RunService")

local ZombieSmooth = {}

local studio = RunService:IsStudio()
local me = game:GetService("Players").LocalPlayer
local RANGE = 160
local DELAY = 0.1 -- how far in the past zombies are drawn (two server ticks of cover)
local EXTRA = 0.15 -- longest stretch carried on past the newest snapshot
local KEEP = 8 -- snapshots kept per zombie
local TURN_RATE = 9 -- boss facing: how fast the drawn yaw follows (1/s)
local TURN_MAX = math.rad(260) -- boss facing: at most this per s (a 90 deg snap reads as a ~0.4 s heavy turn)
local track = setmetatable({}, { __mode = "k" }) -- root -> { snaps = { {t, cf} }, wrote = CFrame? }
local bodies = setmetatable({}, { __mode = "k" }) -- zombie model -> { root, hum }
local NEAR = 15 -- studs: always placed this close, on screen or not (a swing round your side)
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
	RunService:BindToRenderStep("ZombieSmooth", Enum.RenderPriority.First.Value, function()
		local folder = workspace:FindFirstChild("Zombies")
		local cam = workspace.CurrentCamera
		if not folder or not cam then
			return
		end
		local now = os.clock()
		local camCF = cam.CFrame
		local camPos = camCF.Position
		local look = camCF.LookVector
		-- (perf pass 2026-12-03) the parts are looked up once per zombie, and a zombie off the screen (behind or well to
		-- the side, and not right next to you) keeps its snapshots but isn't placed by us (it shows the raw server updates
		-- where nobody looks): placing a 70-part body costs ~0.01 ms each, and its next on-screen frame is placed from
		-- the same snapshots, so nothing shows
		local half = math.rad(cam.FieldOfView * 0.5 * math.max(cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1), 1)) + 0.35
		local cosView = math.cos(math.min(half, math.pi))
		-- (Studio A/B: player attr DevRawZombies leaves walking zombies to Roblox's own smoothing)
		local raw = studio and me:GetAttribute("DevRawZombies") == true
		for _, z in folder:GetChildren() do
			local parts = bodies[z]
			if not parts or not parts.root.Parent then
				local root = z:FindFirstChild("HumanoidRootPart")
				local hum = z:FindFirstChildOfClass("Humanoid")
				if not root or not hum then
					continue
				end
				parts = { root = root, hum = hum }
				bodies[z] = parts
			end
			local root, hum = parts.root, parts.hum
			if z:GetAttribute("Boss") ~= nil then
				local arc = root.Anchored and hum.Health > 0 and leapAt(z)
				if arc then
					root.CFrame = arc
					yaws[root] = yawOf(arc)
				end
				continue
			end
			if raw then
				track[root] = nil
				continue
			end
			local off = root.Position - camPos
			local dist = off.Magnitude
			if hum.Health <= 0 or root.Anchored or z:GetAttribute("Rising") or dist > RANGE then
				track[root] = nil
				continue
			end
			local s = track[root]
			local cf = root.CFrame
			if not s then
				s = { snaps = { { now, cf } } }
				track[root] = s
				continue
			end
			-- a fresh snapshot: the part isn't where we last put it, so the server moved it
			if not s.wrote or (cf.Position - s.wrote.Position).Magnitude > 1e-4 then
				local snaps = s.snaps
				local last = snaps[#snaps]
				if (cf.Position - last[2].Position).Magnitude > 12 then
					-- a teleport (spawn, window climb end): jump there, no blending across it
					s.snaps = { { now, cf } }
					s.wrote = nil
					continue
				end
				table.insert(snaps, { now, cf })
				if #snaps > KEEP then
					table.remove(snaps, 1)
				end
			end
			local snaps = s.snaps
			if #snaps < 2 then
				continue
			end
			local t = now - DELAY
			local out
			if t <= snaps[1][1] then
				out = snaps[1][2]
			else
				for i = #snaps, 2, -1 do
					local a, b = snaps[i - 1], snaps[i]
					if t >= a[1] then
						if t <= b[1] then
							out = a[2]:Lerp(b[2], (t - a[1]) / math.max(b[1] - a[1], 1e-3))
						else
							-- past the newest: carry on along it, briefly
							local over = math.min(t - b[1], EXTRA)
							local span = math.max(b[1] - a[1], 1e-3)
							local v = (b[2].Position - a[2].Position) / span
							out = b[2] + Vector3.new(v.X, 0, v.Z) * over
						end
						break
					end
				end
			end
			if out and (dist < NEAR or off:Dot(look) > dist * cosView) then
				root.CFrame = out
				s.wrote = out
			elseif out then
				-- not placed: what sits there now is the server's (or our last) placement, so only a real update counts
				-- as a fresh snapshot next frame
				s.wrote = cf
			end
		end
	end)
	-- (nothing to undo when a zombie leaves: the server's next update replaces whatever was written)
end

return ZombieSmooth
