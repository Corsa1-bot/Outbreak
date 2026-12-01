-- Smooth zombie motion on screen (user 2026-12-02: "some zombie movement feels choppy, make sure it's always really
-- smooth 60 fps"). The server owns and steers every zombie; their positions reach this client ~40 times a second, so
-- at 60 fps a third of the frames showed a zombie standing still and the next one jumping (measured in Studio: 40 of
-- 120 frames stalled). Every frame, for each live, walking zombie near the camera: when a fresh position has come in
-- it is taken as it is; on the frames in between the body is carried on along its last replicated velocity (at most
-- 0.1 s ahead, flat only, so it never drifts into the floor or through a wall it was stopping at). The next update
-- from the server always wins, so nothing builds up.
local RunService = game:GetService("RunService")

local ZombieSmooth = {}

local RANGE = 140
local AHEAD = 0.1 -- longest stretch carried on without a fresh update
local track = setmetatable({}, { __mode = "k" }) -- root -> { at (what we last wrote / saw), base, vel, t }

function ZombieSmooth.start()
	RunService:BindToRenderStep("ZombieSmooth", Enum.RenderPriority.First.Value, function()
		local folder = workspace:FindFirstChild("Zombies")
		local cam = workspace.CurrentCamera
		if not folder or not cam then
			return
		end
		local now = os.clock()
		local camPos = cam.CFrame.Position
		for _, z in folder:GetChildren() do
			local root = z:FindFirstChild("HumanoidRootPart")
			local hum = z:FindFirstChildOfClass("Humanoid")
			if not root or not hum or hum.Health <= 0 or root.Anchored or z:GetAttribute("Rising")
				or (root.Position - camPos).Magnitude > RANGE then
				track[root or z] = nil
				continue
			end
			local s = track[root]
			local cf = root.CFrame
			if not s or (cf.Position - s.at).Magnitude > 1e-4 then
				-- a fresh position from the server (it differs from what we left there): start from it
				local v = root.AssemblyLinearVelocity
				track[root] = { at = cf.Position, base = cf, vel = Vector3.new(v.X, 0, v.Z), t = now }
				continue
			end
			-- no update this frame: carry on along the last velocity
			local dt = math.min(now - s.t, AHEAD)
			if s.vel.Magnitude < 0.5 then
				continue
			end
			local pos = s.base.Position + s.vel * dt
			root.CFrame = CFrame.new(pos) * cf.Rotation
			s.at = pos
		end
	end)
	-- (nothing to undo when a zombie leaves: the server's next update replaces whatever was written)
end

return ZombieSmooth
