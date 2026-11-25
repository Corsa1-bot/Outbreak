-- Zombies breaking in (server Services/Breakouts): when a spot's Burst attr changes, dust leaks and the ground rumbles,
-- then a puff, chips and a thud as the zombie comes through the floor or drops out of the ceiling.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config.Breakouts)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local LiveWires = require(script.Parent.LiveWires)
local CollectionService = game:GetService("CollectionService")

local DUST = Fx.emitter({
	Texture = "rbxassetid://80766095500800", -- soft puffs (World/Mist)
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
	FlipbookMode = Enum.ParticleFlipbookMode.Random,
	Color = ColorSequence.new(Color3.fromRGB(126, 118, 106)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 4) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.7, 1.4),
	Speed = NumberRange.new(2, 7),
	SpreadAngle = Vector2.new(55, 55),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
	LightInfluence = 1,
	Rate = 0,
})
local rng = Random.new()
local Breakouts = {}

-- slab chips thrown out of the hole
local function chips(at: CFrame, dir: number)
	for _ = 1, 9 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.2, 0.55), rng:NextNumber(0.1, 0.2), rng:NextNumber(0.2, 0.5))
		p.Color, p.Material = Color3.fromRGB(96, 94, 88), Enum.Material.Concrete
		p.CanQuery, p.CanTouch = false, false
		p.CFrame = at * CFrame.new(rng:NextNumber(-1, 1), dir * 0.4, rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-9, 9), dir > 0 and rng:NextNumber(14, 24) or -4, rng:NextNumber(-9, 9))
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12))
		p.Parent = Fx.folder
		task.delay(rng:NextNumber(1.6, 2.4), p.Destroy, p)
	end
end

local function burst(spot: BasePart)
	local up = spot:GetAttribute("Breakout") == "Crack"
	local dir = up and 1 or -1
	local at = spot.CFrame + Vector3.new(0, up and 0.2 or (spot:GetAttribute("Ceiling") or 12) - 0.3, 0)
	local normal = Vector3.new(0, dir, 0)
	Sfx.play("Debris", at.Position)
	for _ = 1, 4 do
		Fx.burst(DUST, at.Position, normal, 3)
		task.wait(Config.Warn / 4)
	end
	Fx.burst(DUST, at.Position, normal, 16)
	for _, m in CollectionService:GetTagged("LiveWires") do
		if (m:GetPivot().Position - at.Position).Magnitude < 3 then
			task.spawn(LiveWires.arc, m)
		end
	end
	Sfx.play("Debris", at.Position)
	chips(at, dir)
end

local function watch(spot: Instance)
	if spot:IsA("BasePart") and spot:GetAttribute("Breakout") then
		spot:GetAttributeChangedSignal("Burst"):Connect(function()
			burst(spot)
		end)
	end
end

function Breakouts.start()
	local spawns = workspace:WaitForChild("Map"):WaitForChild("Level1"):WaitForChild("Spawns")
	spawns.ChildAdded:Connect(watch)
	for _, s in spawns:GetChildren() do
		watch(s)
	end
end

return Breakouts
