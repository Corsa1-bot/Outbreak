-- Safety net for zombie locomotion (user 2026-11-26: "some zombies walk with straight limbs, no pose at all"). The server plays
-- idle / walk / run on each zombie (Zombie/Anim) and those tracks replicate, but a zombie that streams in after its track
-- started can arrive with nothing playing. Twice a second this looks at each zombie near the camera: moving, nothing
-- playing (and not crawling, pouncing or a boss) -> plays the same clip locally until the server's own track shows up.

local Quality = require(script.Parent.Parent.FX.Quality)

local ZombieLoco = {}
local EYE_FAR, EYE_LOW = 70, 30 -- studs

local CLIPS = { Walk = "rbxassetid://616168032", Run = "rbxassetid://616163682" }
local RANGE = 160
local local_ = {} -- humanoid -> { track, name }

local function serverTracks(animator: Animator, mine)
	for _, t in animator:GetPlayingAnimationTracks() do
		if t ~= mine and t.WeightCurrent > 0.05 then
			return true
		end
	end
	return false
end

local function check(z: Model, camPos: Vector3)
	if z:GetAttribute("Boss") or z:GetAttribute("Crawler") then
		return
	end
	local hum = z:FindFirstChildOfClass("Humanoid")
	local root = z:FindFirstChild("HumanoidRootPart")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator or hum.Health <= 0 or not root or (root.Position - camPos).Magnitude > RANGE then
		return
	end
	local mine = local_[hum]
	local leaping = z:GetAttribute("LeapAt") and workspace:GetServerTimeNow() - z:GetAttribute("LeapAt") < 2
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local need = speed > 1 and not leaping and not serverTracks(animator, mine and mine.track)
	if need then
		local name = hum.WalkSpeed > 8 and "Run" or "Walk"
		if not mine or mine.name ~= name then
			if mine then
				mine.track:Stop(0.2)
			end
			local a = Instance.new("Animation")
			a.AnimationId = CLIPS[name]
			local ok, track = pcall(animator.LoadAnimation, animator, a)
			if not ok then
				return
			end
			track:Play(0.25)
			mine = { track = track, name = name }
			local_[hum] = mine
		end
		mine.track:AdjustSpeed(math.clamp(speed / (name == "Run" and 14 or 6), 0.4, 1.6))
	elseif mine then
		mine.track:Stop(0.25)
		local_[hum] = nil
	end
end

function ZombieLoco.start()
	local folder = workspace:WaitForChild("Zombies")
	task.spawn(function()
		while true do
			task.wait(0.5)
			local cam = workspace.CurrentCamera
			local at = cam and cam.CFrame.Position or Vector3.zero
			-- (perf pass 2026-12-03) each zombie's eye light only shines near the camera: a 5-stud glow can't be seen from
			-- further than EYE_FAR, and every live light costs the renderer (a horde = 30+ moving lights). Nearer still
			-- on a low device budget; the neon eyes stay.
			local eyeFar = Quality.low() and EYE_LOW or EYE_FAR
			for _, z in folder:GetChildren() do
				if z:IsA("Model") then
					check(z, at)
					local head = not z:GetAttribute("Boss") and z:FindFirstChild("Head")
					local glow = head and head:FindFirstChildOfClass("PointLight")
					if glow then
						glow.Enabled = (head.Position - at).Magnitude < eyeFar
					end
				end
			end
			for hum in local_ do
				if not hum.Parent then
					local_[hum] = nil
				end
			end
		end
	end)
end

return ZombieLoco
