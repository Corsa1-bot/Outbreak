-- How much short-lived FX this device can afford (user 2026-12-02: "super laggy ... fps saving / device saving").
-- Quality.scale() is 1 at full quality (visuals unchanged) and drops toward 0.35 when the player's graphics slider is
-- low, or, on Automatic, when the frame rate sags (a phone, an old laptop, a horde on screen). Effects use it to cap
-- what they keep alive (casings, blood drops, decals, tracers, voices) and how many particles a burst throws.
local RunService = game:GetService("RunService")

local Quality = {}

local gameSettings = UserSettings():GetService("UserGameSettings")
local me = game:GetService("Players").LocalPlayer
local studio = RunService:IsStudio()

-- graphics slider 1..10 -> budget (Automatic = 0 -> decided by the frame rate below)
local function fromSlider(): number?
	local ok, level = pcall(function()
		return gameSettings.SavedQualityLevel.Value
	end)
	if not ok or level == 0 then
		return nil
	end
	return if level <= 3 then 0.35 elseif level <= 6 then 0.65 else 1
end

-- frame-rate budget: averaged over 2 s windows, with a gap between dropping and recovering so it doesn't flap
local fpsScale = 1
local frames, acc = 0, 0
RunService.Heartbeat:Connect(function(dt)
	frames += 1
	acc += dt
	if acc < 2 then
		return
	end
	local fps = frames / acc
	frames, acc = 0, 0
	if fps < 30 then
		fpsScale = 0.35
	elseif fps < 45 then
		fpsScale = math.min(fpsScale, 0.65)
	elseif fps > 55 then
		fpsScale = math.min(1, fpsScale + 0.35)
	end
end)

-- a slider the player set wins; on Automatic the frame rate decides
-- (Studio: player attr DevQuality = 0.35..1 forces a budget for testing)
function Quality.scale(): number
	local dev = studio and me:GetAttribute("DevQuality")
	if type(dev) == "number" then
		return dev
	end
	return fromSlider() or fpsScale
end

function Quality.low(): boolean
	return Quality.scale() < 0.6
end

-- a cap of `n` at full quality, scaled down (never below `min`, default 1)
function Quality.cap(n: number, min: number?): number
	return math.max(min or 1, math.floor(n * Quality.scale() + 0.5))
end

return Quality
