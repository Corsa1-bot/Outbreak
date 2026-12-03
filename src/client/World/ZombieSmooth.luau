-- Smooth zombie motion on screen. The server owns and steers every zombie; their positions reach each client ~20-40
-- times a second, unevenly (more so in co-op, user 2026-12-02: "zombies are lagging if the other player is rendering
-- them, they need to look the same on both screens at a VERY smooth dynamic"). Guessing ahead along the last velocity
-- (the old way) jittered whenever an update came late or the zombie turned. Now each zombie is drawn a fixed DELAY in
-- the past, blended between the two server snapshots either side of that moment: every client shows the same smooth
-- path, whatever its ping. Only when the snapshots run out (a long stall) is it carried on briefly along the last one.
local RunService = game:GetService("RunService")

local ZombieSmooth = {}

local RANGE = 160
local DELAY = 0.1 -- how far in the past zombies are drawn (two server ticks of cover)
local EXTRA = 0.15 -- longest stretch carried on past the newest snapshot
local KEEP = 8 -- snapshots kept per zombie
local track = setmetatable({}, { __mode = "k" }) -- root -> { snaps = { {t, cf} }, wrote = CFrame? }
local bodies = setmetatable({}, { __mode = "k" }) -- zombie model -> { root, hum }
local NEAR = 15 -- studs: always placed this close, on screen or not (a swing round your side)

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
