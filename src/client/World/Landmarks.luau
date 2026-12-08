-- The Vault Cell landmark's glowing bits (user 2026-12-09: "the pack a punch isnt really standing out"). The parts are
-- built in the place by tools/map/landmarks.luau and tagged with attr LandmarkGlow; this module only colours them:
--   "Vault" (the pendant bulb + its SpotLight, the roof beacon + its light): idle = a slow cycle through the 4 element
--   colours (World/VaultCell's idle look uses the same clock); while the machine works / waits = the chosen element's
--   colour, pulsing faster. Their lights pulse round World/Look's graded brightness (attr GradedBrightness).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.VaultCell)

local Landmarks = {}

local CYCLE = { "Ice", "Electric", "Fire", "Metal" }
local HOLD, BLEND = 3, 1.2 -- s on each colour, s blending to the next

local function el(name: string): Color3
	local e = Config.Elements[name]
	return e and e.Color or Color3.fromRGB(143, 227, 255)
end

-- the idle colour at time t (shared with World/VaultCell so the machine and its dressing change together)
function Landmarks.idleColor(t: number): Color3
	local step = HOLD + BLEND
	local k = (t % (step * #CYCLE)) / step
	local i = math.floor(k)
	local u = math.clamp((k - i) * step - HOLD, 0, BLEND) / BLEND
	u = u * u * (3 - 2 * u)
	return el(CYCLE[i + 1]):Lerp(el(CYCLE[(i + 1) % #CYCLE + 1]), u)
end

local parts = {} -- { part }
local spots = {}

local function scan()
	table.clear(parts)
	table.clear(spots)
	local map = workspace:FindFirstChild("Map")
	for _, d in map and map:GetDescendants() or {} do
		local kind = d:GetAttribute("LandmarkGlow")
		if kind and d:IsA("BasePart") then
			table.insert(parts, { part = d })
			local light = d:FindFirstChildWhichIsA("Light")
			if light then
				table.insert(spots, { light = light, base = light.Brightness })
			end
		end
	end
end

local function machine(): Instance?
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	local bunker = level and level:FindFirstChild("Structure") and level.Structure:FindFirstChild("Bunker")
	return bunker and bunker:FindFirstChild("VaultCell")
end

function Landmarks.start()
	task.spawn(function()
		for _ = 1, 15 do -- (a map without landmarks stops looking after 30 s)
			scan()
			if #parts > 0 then
				break
			end
			task.wait(2)
		end
	end)
	local nextAt = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextAt or #parts == 0 then
			return
		end
		nextAt = now + 1 / 20
		local m = machine()
		local state = m and m:GetAttribute("State")
		local busy = state == "Working" or state == "Ready" or state == "Choosing"
		local col = busy and el(m:GetAttribute("Element") or "") or Landmarks.idleColor(now)
		if state == "Choosing" and not m:GetAttribute("Element") then
			col = Landmarks.idleColor(now * 3)
		end
		local pulse = 0.82 + 0.18 * math.sin(now * (busy and 7 or 1.6))
		-- Neon blooms a pale colour to white (the ice cores read cream): saturate it like the coolant (VaultCell setFill)
		local h, sat = col:ToHSV()
		local vault = Color3.fromHSV(h, math.min(1, sat * 1.5 + 0.25), 0.85 * pulse)
		for _, e in parts do
			e.part.Color = vault
		end
		for _, s in spots do
			-- round World/Look's value once it has graded the light (it may run after the scan)
			local base = s.light:GetAttribute("GradedBrightness") or s.base
			s.light.Color = col
			s.light.Brightness = base * (0.75 + 0.25 * pulse)
		end
	end)
end

return Landmarks
