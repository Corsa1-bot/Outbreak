-- Landmarks that make the Vault Cell and the gunsmith bench stand out and easy to find (user 2026-12-09). The parts are
-- built in the place by tools/map/landmarks.luau and tagged with attr LandmarkGlow; this module only colours them:
--   "Vault" (the pendant bulb + its SpotLight, the roof beacon + its light): idle = a slow cycle through the 4 element
--   colours (World/VaultCell's idle look uses the same clock); while the machine works / waits = the chosen element's
--   colour, pulsing faster. "VaultRing" (a floor image) is still supported but no longer built (read as "too AI").
--   "Gunsmith": the bench sign's neon, a steady glow with a faint neon buzz flicker.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.VaultCell)

local Landmarks = {}

local CYCLE = { "Ice", "Electric", "Fire", "Metal" }
local HOLD, BLEND = 3, 1.2 -- s on each colour, s blending to the next
local GUNSMITH = Color3.fromRGB(255, 92, 48)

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

local parts = {} -- { part, kind, base }
local spots = {}
local rings = {}

local function scan()
	table.clear(parts)
	table.clear(spots)
	table.clear(rings)
	local map = workspace:FindFirstChild("Map")
	for _, d in map and map:GetDescendants() or {} do
		local kind = d:GetAttribute("LandmarkGlow")
		if kind == "VaultRing" then
			local img = d:FindFirstChildWhichIsA("SurfaceGui") and d:FindFirstChildWhichIsA("SurfaceGui"):FindFirstChildWhichIsA("ImageLabel")
			if img then
				table.insert(rings, img)
			end
		elseif kind and d:IsA("BasePart") then
			table.insert(parts, { part = d, kind = kind })
			local light = d:FindFirstChildWhichIsA("Light")
			if light then
				table.insert(spots, { light = light, kind = kind, base = light.Brightness })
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
		-- neon sign buzz: mostly steady, a quick dip now and then
		local buzz = (math.noise(now * 3.1, 0.5) > 0.42) and 0.55 or 1
		local smith = GUNSMITH:Lerp(Color3.new(), 1 - buzz * 0.95)
		for _, e in parts do
			e.part.Color = e.kind == "Gunsmith" and smith or vault
		end
		for _, s in spots do
			s.light.Color = s.kind == "Gunsmith" and Color3.fromRGB(235, 242, 255) or col
			s.light.Brightness = s.kind == "Gunsmith" and s.base or s.base * (0.75 + 0.25 * pulse)
		end
		for _, img in rings do
			img.ImageColor3 = col
			img.ImageTransparency = 0.45 - 0.2 * pulse
		end
	end)
end

return Landmarks
