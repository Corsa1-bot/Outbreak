-- Map 3 (The Lab) containment, the run's foreshadowing clock (research 01 section 3; numbers Config/Lab). Plain helpers
-- driven by Services/Lab (no start of its own):
--   each round start: CONTAINMENT % (Config.Containment) and RESTRAINTS (6 - Config.Clamps snapped) on
--     ReplicatedStorage.Lab attrs Containment / Restraints (client World/Lab draws them on every Board hook), the
--     heartbeat bpm (attr Bpm; client), the round's PA line (Config.RoundPA -> Config/Radio Lab<key>), snapped Clamp
--     hooks get attr Snapped = true (the giant's column: Services/LabCore / the map read it) + news Clamp.
--   breaches (rounds Breach.From..To): a roll per round; at a random Delay into it one open zone breaches: attr Breach =
--     zone + BreachAt (client: alarm + amber tint there), extra zombies, a random unbroken Tank hook in it gets attr
--     Broken = true, the PA once a match.
-- LabContainment.setup(state, news, say) / .reset() / .round(n) / .snap(n) (the Director's cable rip: clamp 2 early) /
--   .calm() (full power: containment goes UP) / .breach(zone?) (Dev)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Lab)
local LabHooks = require(script.Parent.LabHooks)
local Zombies = require(script.Parent.Zombies)
local Unlocks = require(script.Parent.Unlocks)
local Survivors = require(script.Parent.Survivors)

local LabContainment = {}
local state: Instance
local news: (any) -> ()
local say: (string) -> ()
local gen = 0
local snapped = 0
local rng = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

function LabContainment.snap(n: number)
	if n <= snapped then
		return
	end
	for k = snapped + 1, n do
		local c = LabHooks.one("Clamp", "Id", k)
		if c then
			c:SetAttribute("Snapped", true)
		end
		news({ kind = "Clamp", n = k, left = Config.ClampCount - k })
	end
	snapped = n
	state:SetAttribute("Restraints", Config.ClampCount - snapped)
	print(("[LabContainment] clamp %d snapped: RESTRAINTS %d/%d"):format(n, Config.ClampCount - n, Config.ClampCount))
end

function LabContainment.calm()
	local up = Config.Containment[14] or 90
	if (state:GetAttribute("Containment") or 0) < up then
		state:SetAttribute("Containment", up)
	end
end

function LabContainment.breach(zone: number?)
	local B = Config.Breach
	if not zone then
		local open = {}
		for _, z in B.Zones do
			if Unlocks.isOpen(z) then
				table.insert(open, z)
			end
		end
		zone = open[rng:NextInteger(1, math.max(1, #open))]
	end
	if not zone then
		return
	end
	local at = now()
	state:SetAttribute("Breach", zone)
	state:SetAttribute("BreachAt", at)
	news({ kind = "Breach", zone = zone })
	say("Breach")
	local tanks = {}
	for _, t in LabHooks.all("Tank") do
		if not t:GetAttribute("Broken") and (t:GetAttribute("Zone") or 3) == zone then
			table.insert(tanks, t)
		end
	end
	if #tanks > 0 then
		tanks[rng:NextInteger(1, #tanks)]:SetAttribute("Broken", true)
	end
	local n = B.Extra.Base + B.Extra.PerPlayer * math.max(1, #Survivors.list())
	Zombies.extra(n, B.Extra.Gap)
	print(("[LabContainment] BREACH in zone %d: +%d zombies"):format(zone, n))
	task.delay(B.Time, function()
		if state:GetAttribute("BreachAt") == at then
			state:SetAttribute("Breach", nil)
		end
	end)
end

function LabContainment.round(round: number)
	gen += 1
	local my = gen
	state:SetAttribute("Containment", Config.at(Config.Containment, round))
	state:SetAttribute("Bpm", Config.at(Config.Bpm, round))
	LabContainment.snap(Config.snapped(round))
	local pa = Config.RoundPA[round]
	if pa then
		say(pa)
	end
	local B = Config.Breach
	if round >= B.From and round <= B.To then
		local chance = math.min(0.95, B.Chance + B.Grow * (round - B.From))
		if rng:NextNumber() < chance then
			local delay = rng:NextNumber(B.Delay[1], B.Delay[2])
			task.delay(delay, function()
				if my == gen and playing() and workspace:GetAttribute("Round") == round then
					LabContainment.breach()
				end
			end)
		end
	end
end

function LabContainment.reset()
	gen += 1
	snapped = 0
	for _, c in LabHooks.all("Clamp") do
		c:SetAttribute("Snapped", nil)
	end
	for _, t in LabHooks.all("Tank") do
		t:SetAttribute("Broken", nil)
	end
	state:SetAttribute("Containment", Config.Containment[1])
	state:SetAttribute("Restraints", Config.ClampCount)
	state:SetAttribute("Bpm", 0)
	state:SetAttribute("Breach", nil)
	state:SetAttribute("BreachAt", nil)
end

function LabContainment.setup(st: Instance, newsFn, sayFn)
	state, news, say = st, newsFn, sayFn
end

return LabContainment
